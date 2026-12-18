#!/bin/bash
# Build the opt-in release asset of this repository: Blender 2.79's OCIO configuration as Natron
# 2.5 bundled it (the "blender" folder, with its Filmic and film-response looks), plus a README.
#
#   tools/make-release-assets.sh [-r REF] TAG OUTDIR
#
# TAG names the asset (OpenColorIO-Configs-blender-TAG.zip); REF is the commit whose "blender"
# folder is archived (default: TAG). The archive is made with "git archive", so it holds the
# committed files only and the same REF always gives the same bytes. OUTDIR also receives
# SHA256SUMS. Nothing is uploaded.
set -euo pipefail

usage() {
    echo "usage: $0 [-r REF] TAG OUTDIR" >&2
    exit 2
}

ref=""
while getopts "r:" opt; do
    case "$opt" in
        r) ref="$OPTARG" ;;
        *) usage ;;
    esac
done
shift $((OPTIND - 1))
[ $# -eq 2 ] || usage
tag="$1"
outdir="$2"
ref="${ref:-$tag}"

repo="$(git -C "$(dirname "$0")/.." rev-parse --show-toplevel)"
commit="$(git -C "$repo" rev-parse --verify "$ref^{commit}")"
mkdir -p "$outdir"
outdir="$(cd "$outdir" && pwd)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/ocio-assets.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

asset="OpenColorIO-Configs-blender-$tag.zip"

cat > "$tmp/README.md" <<README
# Blender 2.79's OpenColorIO configuration, as bundled with Natron 2.5

This archive holds the \`blender\` OpenColorIO (OCIO) configuration that Natron 2.5 bundled and
used by default (earlier versions of Natron had earlier forms of it). Natron 2.6 bundles a
smaller default configuration instead, so a project made with \`blender\` (its Filmic views, its
film looks, or any of its colour spaces) needs this configuration to render as before. It comes
from tag \`$tag\` (commit \`$commit\`) of https://github.com/NatronGitHub/OpenColorIO-Configs.

## Using it with Natron

Unzip the archive; it creates a \`blender\` folder. Then do one of these:

- In Natron's Preferences, Color Management page, set "OpenColorIO configuration" to
  "Custom config" and "Custom OpenColorIO configuration file" to \`blender/config.ocio\` in the
  folder where you unzipped it, and restart Natron.
- Set the \`OCIO\` environment variable to the full path of \`blender/config.ocio\` before starting
  Natron (for example \`OCIO=/path/to/blender/config.ocio Natron\`).
- On Linux and Windows, unzip it into the \`Resources/OpenColorIO-Configs\` folder of Natron's
  installation: "blender" then appears again in the "OpenColorIO configuration" menu, and a
  preference that names it works as in Natron 2.5. Don't do this on macOS: changing the
  application bundle breaks its code signature; use one of the first two ways instead.

A project made with Natron 2.5's \`natron\` configuration (not with \`blender\`) may read a
film-response curve by its path, for example in an OCIOFileTransform node, as
\`[OCIO]/luts/film_response/kodak_gold_100.spi1d\`: Natron 2.5's \`natron\` folder had a copy of
these 67 curves, and Natron 2.6's no longer has. Either keep the \`natron\` configuration (15 of
its 16 colour spaces don't exist in \`blender\`) and replace that path in the node by the full
path of \`blender/luts/film_response/kodak_gold_100.spi1d\` in the unzipped folder, where the
files and their names are the same; or download Natron 2.5.0's configurations,
https://github.com/NatronGitHub/OpenColorIO-Configs/archive/refs/tags/Natron-v2.5.tar.gz, extract
it and set the OpenColorIO configuration as above to
\`OpenColorIO-Configs-Natron-v2.5/natron/config.ocio\` in the extracted folder. A project made
with \`blender\` needs nothing more than the steps above, which make \`[OCIO]\` the folder of
this configuration.

Other OCIO applications can use it through \`\$OCIO\` or their own setting. It needs OpenColorIO
2.0 or newer.

## What it contains

- \`config.ocio\`: the configuration. Its displays are sRGB, DCI-P3, Rec709, XYZ and None, with
  the Default, Filmic, RRT, Film, Log, False Color, DCI and Raw views.
- \`filmic/\`: the Filmic look-up tables, and \`luts/\`: the other look-up tables, the
  film-response curves of the film looks included (\`luts/film_response/\`).
- 74 looks: 7 Filmic contrast looks ("Filmic - Very High Contrast" to "Filmic - Very Low
  Contrast") and 67 film-response looks ("Agfa Agfacolor Futura 100" to "Kodak Gold 100" and
  others). The film looks clamp scene-linear values above 1.
- \`ocio-license.txt\`: the licence that the configuration's header refers to.

## Origin

- The configuration is Blender 2.79's (Blender commit 34389999b2da, June 2017, Troy Sobotka's
  Filmic configuration), from
  https://github.com/blender/blender/tree/8ef39d5c882896bd75e0d4d17fb3e3d4710fc768/release/datafiles/colormanagement,
  with camera log colour spaces (lgf, Cineon, Panalog, REDLog, ViperLog, AlexaV3LogC, PLogLin,
  SLog, SLog1 to SLog3, CLog, V-Log, Protune) and the \`color_timing\` and \`compositing_log\`
  roles added for Natron. Since then it has moved to the OCIO 2 file format and gained an
  ACES2065-1 colour space, the \`aces_interchange\` role and a few aliases of existing colour
  spaces, none of which changes the output of an existing colour space, view or look.
- The look-up tables of the Cineon, Panalog, REDLog, ViperLog, AlexaV3LogC, PLogLin and SLog
  colour spaces are those of the nuke-default configuration of Sony Pictures Imageworks,
  https://github.com/imageworks/OpenColorIO-Configs (the same files).
- The film-response looks are those that Blender 2.69 added in 2013 and removed in Blender 2.80.
  Their curves are the Database of Response Functions (DoRF) of Columbia University's CAVE lab,
  https://www.cs.columbia.edu/CAVE/software/softlib/dorf.php (M. D. Grossberg and S. K. Nayar,
  "What is the space of camera response functions?", CVPR 2003).

## Licence

- The configuration file, the Filmic look-up tables and the other look-up tables of Blender 2.79
  are part of Blender's source tree, which Blender distributes under the GNU General Public
  License (Blender 2.79's COPYING). Filmic is credited to Troy James Sobotka in the
  configuration's header and states no licence of its own.
- The configuration's header refers to \`ocio-license.txt\`, a BSD-style licence of Sony Pictures
  Imageworks; this copy comes from Blender 2.79's \`release/text/ocio-license.txt\`. The Sony
  Pictures Imageworks configurations repository itself states no licence.
- No licence is stated for the DoRF curves, neither by their source nor by Blender.
README

# Tracked files of the blender folder at REF, minus the two files that only record its history;
# the README goes into the same folder (git archive uses the last --prefix before each --add-file).
git -C "$repo" archive --format=zip -9 \
    --prefix=blender/ --add-file="$tmp/README.md" --prefix= \
    -o "$outdir/$asset" "$commit" -- blender \
    ':!blender/config.ocio.orig' ':!blender/config.ocio.patch'

(cd "$outdir" && shasum -a 256 "$asset" > SHA256SUMS)
cat "$outdir/SHA256SUMS"
